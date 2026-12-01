return {
	mod_name = { en = "Loadout Vault", pl = "Sejf zestawów" },
	mod_description = {
		en = "Saves a copy of an operative's whole loadout - weapons, curios, cosmetics and talent points - so "
			.. "you can put any of it back later. Backups live in the game's own save data, so they survive "
			.. "restarts, and you can restore one from the vault window or straight from the mod options.",
		pl = "Zapisuje kopię całego zestawu operatora: broni, ciekawostek, elementów kosmetycznych i punktów talentów. Kopie są przechowywane w danych zapisu gry, przetrwają restart i można je później przywrócić z okna sejfu lub z opcji moda.",
	},

	-- Window
	vault_title = { en = "Loadout Vault", pl = "Sejf zestawów" },
	vault_subtitle = {
		en = "This screen contains your backups for the currently selected operative. Reapplying will update "
			.. "the currently selected loadout to match the backup.",
		pl = "Tutaj są kopie wybranego operatora. Przywrócenie kopii zmienia aktualnie wybrany zestaw tak, aby odpowiadał zapisowi.",
	},
	vault_empty = {
		en = "No backups yet. Press Back Up to save this operative's current loadout.",
		pl = "Brak kopii. Wybierz Zapisz kopię, aby zachować aktualny zestaw operatora.",
	},
	vault_page = { en = "Page %d of %d" , pl = "Strona %d z %d" },
	vault_prev = { en = "Previous", pl = "Poprzednia" },
	vault_next = { en = "Next", pl = "Następna" },
	vault_new = { en = "Back Up", pl = "Zapisz kopię" },
	vault_apply = { en = "Reapply", pl = "Przywróć" },
	vault_delete = { en = "Delete", pl = "Usuń" },
	vault_rename = { en = "Rename", pl = "Zmień nazwę" },
	vault_export = { en = "Export Code", pl = "Eksportuj kod" },
	vault_import = { en = "Import Code", pl = "Importuj kod" },
	vault_close = { en = "Close", pl = "Zamknij" },
	-- What each button under the list does, shown in a box over the button row while the mouse is on it.
	vault_new_tip = { en = "Stores an operative's current loadout (gear and talents) as a new backup." , pl = "Zapisuje aktualny zestaw operatora (ekwipunek i talenty) jako nową kopię." },
	vault_apply_tip = {
		en = "Applies the selected backup to the operative's currently selected loadout.",
		pl = "Przywraca wybraną kopię do aktualnie wybranego zestawu operatora.",
	},
	vault_delete_tip = { en = "Removes the selected backup." , pl = "Usuwa wybraną kopię." },
	vault_rename_tip = { en = "Renames the selected backup." , pl = "Zmienia nazwę wybranej kopii." },
	vault_export_tip = {
		en = "Generates the selected backup as a code that can then be shared and imported.",
		pl = "Tworzy kod wybranej kopii, który można udostępnić i zaimportować.",
	},
	vault_import_tip = { en = "Import a generated backup code that will be added to your backup list." , pl = "Importuje przygotowany kod zestawu i dodaje go do listy kopii." },
	vault_close_tip = { en = "Closes the window." , pl = "Zamyka okno." },
	vault_nothing_selected = { en = "Nothing selected." , pl = "Nic nie wybrano." },
	vault_stored_at = { en = "Stored %s" , pl = "Zapisano %s" },
	vault_stored_unknown = { en = "Stored earlier" , pl = "Zapisano wcześniej" },
	vault_class = { en = "Operative class: %s" , pl = "Klasa operatora: %s" },
	vault_counts = { en = "Items: %d - Talent points: %d" , pl = "Przedmioty: %d - punkty talentów: %d" },
	vault_unknown_item = { en = "Unknown Item" , pl = "Nieznany przedmiot" },
	-- The classes with two trees (the broker's talents and its Stimm Lab) get a button over the tree that
	-- names the one a press would show instead.
	tree_talents = { en = "Talents" , pl = "Talenty" },
	tree_stimm_lab = { en = "Stimm Lab" , pl = "Laboratorium stimmów" },
	tree_switch_to = { en = "Switch to %s" , pl = "Przełącz na %s" },

	-- The role each gear row on the right stands for.
	slot_role_melee = { en = "Melee" , pl = "Broń wręcz" },
	slot_role_ranged = { en = "Ranged" , pl = "Broń dystansowa" },
	slot_role_curio_1 = { en = "Curio 1" , pl = "Ciekawostka 1" },
	slot_role_curio_2 = { en = "Curio 2" , pl = "Ciekawostka 2" },
	slot_role_curio_3 = { en = "Curio 3" , pl = "Ciekawostka 3" },

	group_weapons = { en = "Weapons" , pl = "Bronie" },
	group_curios = { en = "Curios" , pl = "Ciekawostki" },

	-- Options. A label that names an option, a button or a section is written in title case, the way the
	-- game writes its own ("Open the Vault"); a sentence - a tooltip, a message, a popup body - is not.
	open_vault = { en = "Open the Vault", pl = "Otwórz sejf" },
	open_vault_description = {
		en = "The key that opens and closes the Loadout Vault window. You can change it here whenever you like.",
		pl = "Klawisz otwierający i zamykający sejf zestawów. Możesz go tu zmienić w dowolnym momencie.",
	},

	-- A group's own title is localized from its setting_id, so this has to match the id in the option file.
	backups = { en = "Backups", pl = "Kopie zapasowe" },
	hotkey_backup = { en = "Backup Loadout", pl = "Zapisz kopię zestawu" },
	hotkey_backup_description = {
		en = "Saves a copy of everything this operative is wearing and every talent point spent, and adds it "
			.. "to the top of the vault list, without opening the vault window.",
		pl = "Zapisuje kopię wyposażenia operatora i rozdanych punktów talentów na górze listy sejfu bez otwierania okna.",
	},
	hotkey_restore = { en = "Reapply Loadout", pl = "Przywróć zestaw" },
	hotkey_restore_description = {
		en = "Puts the newest backup back on this operative without opening the vault window.",
		pl = "Przywraca najnowszą kopię zestawu operatora bez otwierania okna sejfu.",
	},
	hotkey_delete_all = { en = "Delete All Key", pl = "Usuń wszystkie - klawisz" },
	hotkey_delete_all_description = {
		en = "The key that deletes every backup this operative has, after a confirmation.",
		pl = "Klawisz usuwający wszystkie kopie operatora po potwierdzeniu.",
	},
	max_backups = { en = "Backups Kept per Operative", pl = "Liczba kopii na operatora" },
	max_backups_description = {
		en = "How many backups to keep. Once the list is full, saving a new one drops the oldest.",
		pl = "Liczba przechowywanych kopii. Gdy lista jest pełna, nowa kopia zastępuje najstarszą.",
	},

	behaviour = { en = "What a Backup Covers", pl = "Zakres kopii" },
	include_talents = { en = "Store Talent Points", pl = "Zapisuj punkty talentów" },
	include_talents_description = {
		en = "Saves the operative's spent talent points along with their gear. A backup with no talent points "
			.. "never touches your tree when you reapply it.",
		pl = "Zapisuje rozdane punkty talentów razem z ekwipunkiem. Kopia bez talentów nie zmienia drzewa podczas przywracania.",
	},
	include_cosmetics = { en = "Store Cosmetics", pl = "Zapisuj kosmetykę" },
	include_cosmetics_description = {
		en = "Saves your head, body, accessory, portrait, insignia, title and emote choices, along with your "
			.. "weapons and curios.",
		pl = "Zapisuje elementy wyglądu głowy, ciała, akcesoria, portret, insygnia, tytuł i emotki, razem z bronią i ciekawostkami.",
	},
	restore_talents = { en = "Put Talent Points Back", pl = "Przywracaj punkty talentów" },
	restore_talents_description = {
		en = "Puts the saved talent points back. If the talent tree has changed since the backup was made, "
			.. "your points are left alone and a message will tell you.",
		pl = "Przywraca zapisane punkty talentów. Jeśli drzewo zmieniło się od utworzenia kopii, punkty pozostaną nienaruszone i pojawi się komunikat.",
	},
	confirm_apply = { en = "Ask Before Reapplying", pl = "Pytaj przed przywróceniem" },
	confirm_apply_description = {
		en = "Asks for confirmation before a backup replaces the operative's current loadout.",
		pl = "Pyta o potwierdzenie, zanim kopia zastąpi aktualny zestaw operatora.",
	},
	show_notifications = { en = "Show Messages", pl = "Pokazuj komunikaty" },
	show_notifications_description = {
		en = "Sends a message for each save, each reapply and anything that could not be put back.",
		pl = "Wyświetla komunikaty o zapisaniu i przywróceniu kopii oraz o elementach, których nie udało się odzyskać.",
	},
	debug_logging = { en = "Write a Debug Log", pl = "Zapisuj log diagnostyczny" },
	debug_logging_description = {
		en = "Writes what the mod does to the game log. Handy when reporting a problem.",
		pl = "Zapisuje działanie moda w logu gry. Przydatne podczas zgłaszania problemów.",
	},

	-- Confirmation
	popup_apply_title = { en = "Reapply this backup?" , pl = "Przywrócić tę kopię?" },
	popup_apply_text = {
		en = "This operative's current gear and talent points will be replaced with the ones saved in \"%s\".",
		pl = "Aktualny ekwipunek i punkty talentów operatora zostaną zastąpione danymi z kopii „%s”.",
	},
	popup_delete_title = { en = "Delete this backup?" , pl = "Usunąć tę kopię?" },
	popup_delete_text = { en = "\"%s\" will be removed from the vault. This can't be undone." , pl = "Kopia „%s” zostanie usunięta z sejfu. Tej operacji nie można cofnąć." },
	popup_delete_all_title = { en = "Delete every backup?" , pl = "Usunąć wszystkie kopie?" },
	popup_delete_all_text = {
		en = "All %d backups for this operative will be removed. This can't be undone.",
		pl = "Wszystkie kopie operatora (%d) zostaną usunięte. Tej operacji nie można cofnąć.",
	},
	popup_rename_title = { en = "Rename this backup" , pl = "Zmień nazwę kopii" },
	popup_rename_text = {
		en = "This backup is called \"%s\". Type a new name for it below.",
		pl = "Ta kopia ma nazwę „%s”. Wpisz nową nazwę poniżej.",
	},
	popup_rename = { en = "Rename" , pl = "Zmień nazwę" },
	popup_rename_confirm_title = { en = "Apply this name?" , pl = "Zastosować nową nazwę?" },
	popup_rename_confirm_text = { en = "\"%s\" will be renamed to \"%s\"." , pl = "Nazwa „%s” zostanie zmieniona na „%s”." },
	popup_import_title = { en = "Import a loadout code" , pl = "Importuj kod zestawu" },
	popup_import_text = {
		en = "Paste a code into the field below, then press Import. The loadout it holds is added to the "
			.. "vault as a new backup - nothing about your current loadout changes until you reapply it. A "
			.. "code only works for the class it was made for: the gear it names and the talent tree it used "
			.. "only exist for that class, so a code from another class will not work.",
		pl = "Wklej kod w pole poniżej i wybierz Importuj. Zapisany w nim zestaw zostanie dodany do sejfu jako nowa kopia - aktualny zestaw pozostanie bez zmian do momentu przywrócenia. Kod działa tylko dla klasy, dla której go utworzono: jej przedmioty i drzewo talentów nie są dostępne dla innych klas.",
	},
	popup_import = { en = "Import" , pl = "Importuj" },
	popup_confirm = { en = "Confirm", pl = "Potwierdź" },
	popup_cancel = { en = "Cancel", pl = "Anuluj" },

	-- Notifications
	notify_saved = { en = "Loadout backed up as \"%s\"." , pl = "Zapisano kopię zestawu jako „%s”." },
	notify_deleted = { en = "Backup \"%s\" deleted." , pl = "Usunięto kopię „%s”." },
	notify_deleted_all = { en = "All %d backups were deleted." , pl = "Usunięto wszystkie kopie (%d)." },
	notify_nothing_to_delete = { en = "There are no backups to delete." , pl = "Brak kopii do usunięcia." },
	notify_applied = { en = "Loadout reapplied from \"%s\"." , pl = "Przywrócono zestaw z kopii „%s”." },
	notify_missing = { en = "%d item(s) are no longer owned, so those slots were left untouched." , pl = "Nie posiadasz już %d przedmiotów; te miejsca wyposażenia pozostały bez zmian." },
	-- One per action: a message shared by two of them can only name one.
	notify_no_character = { en = "No operative is loaded, so there is nothing to save." , pl = "Nie wczytano operatora, więc nie można niczego zapisać." },
	notify_no_character_reapply = { en = "No operative is loaded, so there is nothing to reapply." , pl = "Nie wczytano operatora, więc nie można przywrócić zestawu." },
	notify_no_save = { en = "The game's save data isn't ready yet. Try again in a moment." , pl = "Dane zapisu gry nie są jeszcze gotowe. Spróbuj ponownie za chwilę." },
	notify_no_backups = { en = "There are no backups to reapply yet." , pl = "Brak kopii do przywrócenia." },
	notify_not_allowed = { en = "You can only change loadouts in the Mourningstar, the training grounds or the menus." , pl = "Zestawy można zmieniać tylko na Morningstar, w obszarze treningowym lub w menu." },
	notify_failed = { en = "The loadout couldn't be reapplied." , pl = "Nie udało się przywrócić zestawu." },
	notify_talents_skipped = {
		en = "The talent tree has changed since this backup was made, so your talent points were left alone.",
		pl = "Drzewo talentów zmieniło się od utworzenia kopii, więc punkty talentów pozostawiono bez zmian.",
	},
	notify_rename_empty = { en = "Type a new name for the backup first." , pl = "Najpierw wpisz nową nazwę kopii." },
	notify_rename_unavailable = {
		en = "This build can't show the Rename prompt, so the backup keeps its name.",
		pl = "Ta wersja nie może wyświetlić okna zmiany nazwy, więc kopia zachowa dotychczasową nazwę.",
	},
	notify_renamed = { en = "Backup renamed to \"%s\"." , pl = "Zmieniono nazwę kopii na „%s”." },

	-- Codes
	code_default_name = { en = "Imported Loadout", pl = "Zaimportowany zestaw" },
	notify_exported = {
		en = "The code for \"%s\" is on your clipboard (%d characters). Paste it anywhere you want to keep it "
			.. "or send it from.",
		pl = "Kod kopii „%s” jest w schowku (%d znaków). Wklej go w bezpiecznym miejscu albo wyślij.",
	},
	notify_exported_file = {
		en = "The clipboard wasn't available, so the code for \"%s\" was saved to %s.",
		pl = "Schowek był niedostępny, więc kod kopii „%s” zapisano do %s.",
	},
	notify_export_failed = { en = "The code couldn't be created." , pl = "Nie udało się utworzyć kodu." },
	notify_imported = { en = "Backup \"%s\" imported." , pl = "Zaimportowano kopię „%s”." },
	notify_pick_backup = { en = "Pick a backup on the left first." , pl = "Najpierw wybierz kopię na liście po lewej." },
	notify_code_empty = { en = "Paste a code into the field first." , pl = "Najpierw wklej kod w pole." },
	notify_code_bad = { en = "That isn't a Loadout Vault code." , pl = "To nie jest kod Sejfu zestawów." },
	notify_code_damaged = {
		en = "That code is incomplete or got changed along the way. Copy the whole thing and try again.",
		pl = "Kod jest niekompletny lub został zmieniony. Skopiuj go w całości i spróbuj ponownie.",
	},
	notify_code_version = {
		en = "That code was made by a different version of the mod, so this build can't read it.",
		pl = "Kod pochodzi z innej wersji moda i ta wersja nie może go odczytać.",
	},
	notify_code_class = {
		en = "That code was made for a %s, so it can't be used on another class.",
		pl = "Kod jest przeznaczony dla klasy %s i nie może być użyty dla innej klasy.",
	},
	notify_code_unavailable = { en = "This build can't show the import prompt." , pl = "Ta wersja nie może wyświetlić okna importu." },
	notify_view_failed = { en = "The Loadout Vault window couldn't be opened." , pl = "Nie udało się otworzyć okna Sejfu zestawów." },
	notify_view_unavailable = {
		en = "The Loadout Vault window isn't registered, so it can't be opened. The mod log will say why.",
		pl = "Okno Sejfu zestawów nie zostało zarejestrowane i nie może zostać otwarte. Szczegóły znajdziesz w logu moda.",
	},
}
