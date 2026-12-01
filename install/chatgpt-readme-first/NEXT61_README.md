# NEXT61 — optymalizacja współdzielonych ścieżek

- Core: walidacja skalarów na publikacji, bez ponownej klasyfikacji w prywatnych kopiach dostarczanych odbiorcom; izolacja kopii zachowana.
- ContextProvider: jeden odczyt zegara na get(), bez ponownego synchronizowania ramki w zagnieżdżonym odczycie gracza; sprawdzenia jednostki, invalidacja i odczyty fresh zachowane.
- FeatureBridge: bez tabeli wartości zwrotnych przy update, bez zbędnego wyliczenia budżetu na ścieżce kolejki, stabilny callback dla aktualnego budżetu.
- DamageEvidence44: odczyt rejestru DMF tylko dla kandydatów odpowiedniego odbiorcy, bez zmiany klasyfikacji lub identyfikacji raportów.
- Support: brak odczytu tożsamości lokalnego gracza, kiedy skan obejmuje wszystkich graczy niezależnie od tej tożsamości.

Nie zmieniono zasad uczenia, ekonomii, ustawień, historycznych danych, kolejności modów, bibliotek ani binariów. Nie przywrócono usuniętej telemetrii. Wydanie jest kandydatem PARTIAL, nie potwierdzeniem pełnej globalnej deduplikacji ani testem LIVE. Szczegółowe dowody i ograniczenia w osobnym archiwum walidacyjnym.
