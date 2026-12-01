# Smart Family NEXT24 — instalacja

Wydanie z 21 listopada 2026 r., oparte bezpośrednio na produkcyjnym NEXT23.
Status: kandydat do LIVE, zweryfikowany źródłowo i offline. Nie przeprowadzono
uruchomienia Darktide NEXT24 ani potwierdzenia efektów przez serwer.

## Instalacja

1. Zamknij Darktide i zachowaj kopię obecnej instalacji oraz własnych ustawień.
2. Rozpakuj pełne archiwum. Skopiuj zawartość katalogu
   `MODPACK_HOTFIX146_27_VALUE_BASED_MELEE_COOPERATIVE_TURN_IO_PL_FULL_INSTALL`
   do istniejącego katalogu gry, zgodnie ze strukturą używaną przez NEXT23.
   Nadpisz dostarczane pliki; nie twórz dodatkowego katalogu nadrzędnego w grze.
3. Zachowaj dołączony `mods/mod_load_order.txt`. Jego bajty i kolejność są takie
   same jak w NEXT23. Loader, binaria i wszystkie pozostałe mody również zachowano.
4. Ustawień użytkownika nie zmieniono. SmartAbilities ma wersję 4.7.10.50,
   SmartCombatCore 4.7.10.51, SmartPetCommander 4.7.10.50. Pozostałe wersje są takie jak w NEXT23.
5. Po uruchomieniu sprawdź marker `SMART FAMILY NEXT24 — SmartAbilities`.
   W osobnym ZIP-ie walidacyjnym znajduje się plan krótkiej sesji LIVE.

## Zmiany

SmartAbilities odświeża native admission bezpośrednio przed wejściem, pilnuje
epoki i zegarów, rozróżnia wejście, start akcji, zużycie zasobu i efekt. Assail
korzysta z czasu fixed; Syringe używa natywnego wield_4 i auto_use. Poprawiono
proaktywne USE/SAVE, świeżość zasobów, quick-G ACK, lokalną atrybucję, cleanup,
manualny ruch myszy przy auto G oraz źródłowy odczyt fuse. Dawne niejednoznaczne
wagi nie wpływają na nowy kontekst uczenia. Usunięto zbędny preflight w obserwacji.

Jedyna funkcjonalna zmiana Core to resolver literalnego wejścia G dla Force Field
w SmartCombatAbilityCompatibility; przeszła CORE-B i trzy ścisłe RED→GREEN.
SmartPetCommander ma tylko reset własnego stanu detonacji po zmianie zegara,
ponieważ stary G HOLD/busy blokował również Abilities (N24-PET-001, trzy RED→GREEN).
SmartMelee, SmartAiming, SmartDefense i SmartOverloads pozostały bajtowo identyczne.
Nie ma nowego właściciela wejść, kamery ani czasu.

## Diagnostyka opcjonalna

`smartabilities_native_bridge146` odczytuje istniejący bufor 48 zdarzeń.
`smartabilities_native_bridge146 on` włącza szczegóły do końca sesji lub do `off`.
`smartabilities_native_bridge146 off` wyłącza szczegóły. Domyślnie są wyłączone.
INPUT_ACCEPTED oznacza zatwierdzenie zapisu w istniejącej ścieżce wejść, nie
potwierdzenie trafienia. RESOURCE_SPENT i LOCAL_ONLY nie oznaczają efektu serwera.

## Weryfikacja

Manifest SHA-256 obejmuje wszystkie pliki instalatora poza samym manifestem.
Oddzielna walidacja zawiera run_next24.py: 1464 zachowane asercje i 311 nowych,
łącznie 1775 PASS offline. Nie jest to 1775 testów LIVE ani 56 wykonanych zdolności.
Nie kopiuj walidacji do instalacji gry. Do cofnięcia wydania użyj zachowanej
pełnej kopii NEXT23, ponieważ NEXT24 zmienia SmartAbilities, jeden resolver Core
oraz reset własnego stanu PetCommander.
