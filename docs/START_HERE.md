# Praca na gałęzi offline-142

Repozytorium [SmartTide](https://github.com/S1NNR916/SmartTide/tree/offline-142) zawiera bieżący stan projektu. Gałąź powstała z `offline-139`. Tag `archive/offline-139` zachowuje wcześniejszy stan. Pozostałe historyczne gałęzie mają tagi `archive/…`.

## Wybór wersji

- `aeffb684` zawiera import 12 679 plików z paczki OFF142 po usunięciu katalogu opakowującego. SHA-256 po połączeniu trzech części w kolejności 001, 002, 003 wynosi `e298159c83711b964ed14ab8d26d8a2290b34136f21b77f43b6ae54157a3e9a7`.
- `offline-142` zawiera także późniejsze zmiany bojowe. Nowe zmiany trafiają na tę gałąź w osobnych commitach. Katalog `install/` zawiera pliki instalacyjne z zachowaniem ścieżek względem katalogu gry. Źródła odniesienia i narzędzia walidacji pozostają poza instalacją.
- Metadane wydania B18, pliki `SMM_143_SOURCE_*` i [raport OFF142](IMPLEMENTATION_REPORT.md) opisują stan historyczny. Do weryfikacji kodu rozwojowego użyj identyfikatora commitu i manifestów instalacji.

## Kontrola przed testami

Z katalogu repozytorium w środowisku Bash z Pythonem 3, biblioteką Lua 5.4 i GNU coreutils można wykonać poniższe polecenia. Nie wymagają połączenia z kontem gracza.

```sh
git status -sb
(cd install && sha256sum --strict --quiet -c ../OFFLINE142_INSTALLATION_MANIFEST_SHA256.txt)
(cd native_source/Darktide-Source-Code-1.14.3 && sha256sum --strict --quiet -c ../../validation/manifests/CURRENT_NATIVE_FILES_SHA256.txt)
python3 validation/harness/lua54.py compile install
python3 -B validation/harness/check142.py
```

[Raport bojowy](COMBAT142.md) opisuje zakres testów i ograniczenia. Przed testem w grze zachowaj ustawienia gracza. Osobno sprawdź stan opcji gwizdka Cybermastiffa i celowania melee. Zapisane wyłączenie gwizdka nadal obowiązuje.

## BetterInventory

Dla standardowego craftingu, Mastery i progresji Power obowiązuje minimum 50 000 kredytów, 0 plasteelu i 0 diamantyny. Polityki zakupów i wyjątki pozostają bez zmian. Automatyczna konfiguracja perków i błogosławieństw od Power 400 w operacji H40 wymaga potwierdzenia w grze. Oryginalny Auto Crafter zachowuje dotychczasowy próg maksymalny. Automatyzacja może usuwać przedmioty i wydawać waluty. Nie używaj konta do walidacji offline.
