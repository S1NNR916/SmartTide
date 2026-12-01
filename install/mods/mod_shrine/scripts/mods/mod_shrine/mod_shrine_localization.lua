local localization = {
    mod_name = {
        en = "{#color(238,194,72)} ModShrine{#reset()}",
    },
    mod_description = {
        en = "Automatic settings protection, Known Good recovery, and protected mod archives.",
    },

    show_notifications = {
        en = "Show Backup Notifications",
    },
    show_notifications_description = {
        en = "Show confirmations and important ModShrine protection alerts.",
    },

    auto_backup_enabled = {
        en = "Automatic Backups",
    },
    auto_backup_enabled_description = {
        en = "Check for meaningful configuration or mod-roster changes when Mod Options closes and after startup.",
    },

    auto_backup_limit = {
        en = "Automatic Backup Limit",
    },
    auto_backup_limit_description = {
        en = "Maximum automatic snapshots to keep. Manual, incident, and Known Good backups are never pruned automatically.",
    },

    show_missing_mod_rows = {
        en = "Show Missing / Retired Mod Actions",
    },
    show_missing_mod_rows_description = {
        en = "Show contextual actions only when a remembered mod is missing or retired. Missing mod archives remain protected automatically.",
    },

    show_advanced_tools = {
        en = "Show Advanced Tools",
    },
    show_advanced_tools_description = {
        en = "Show manual backup, Known Good replacement, roster export, vault access, and detailed diagnostics. Off by default to keep the normal workflow simple.",
    },

    auto_limit_5 = { en = "5" },
    auto_limit_10 = { en = "10" },
    auto_limit_20 = { en = "20" },
    auto_limit_50 = { en = "50" },
    auto_limit_100 = { en = "100" },
}


-- JPL-POLISH-MENU-OVERRIDES
local _jpl_pl = {
	["auto_backup_enabled"] = "Automatyczne kopie zapasowe",
	["auto_backup_enabled_description"] = "Sprawdzaj istotne zmiany konfiguracji lub listy modów po zamknięciu Opcji modów i po uruchomieniu.",
	["auto_backup_limit"] = "Limit automatycznych kopii",
	["auto_backup_limit_description"] = "Maksymalna liczba automatycznych migawek do zachowania. Kopie ręczne, incydentowe i Known Good nigdy nie są automatycznie usuwane.",
	["auto_limit_10"] = "10",
	["auto_limit_100"] = "100",
	["auto_limit_20"] = "20",
	["auto_limit_5"] = "5",
	["auto_limit_50"] = "50",
	["mod_description"] = "Automatyczna ochrona ustawień, odzyskiwanie znanej dobrej konfiguracji i chronione archiwa modów.",
	["mod_name"] = "{#color(238,194,72)} ModShrine{#reset()}",
	["show_advanced_tools"] = "Pokaż narzędzia zaawansowane",
	["show_advanced_tools_description"] = "Pokazuje ręczną kopię zapasową, zastąpienie Known Good, eksport listy modów, dostęp do skarbca i szczegółową diagnostykę. Domyślnie wyłączone, aby zwykły sposób pracy pozostał prosty.",
	["show_missing_mod_rows"] = "Pokaż akcje dla brakujących / wycofanych modów",
	["show_missing_mod_rows_description"] = "Pokazuj akcje kontekstowe tylko wtedy, gdy zapamiętany mod jest brakujący lub wycofany. Archiwa brakujących modów nadal są automatycznie chronione.",
	["show_notifications"] = "Pokaż powiadomienia kopii zapasowych",
	["show_notifications_description"] = "Pokazuj potwierdzenia i ważne alerty ochrony ModShrine.",
}
for _id, _text in pairs(_jpl_pl) do
	local _entry = localization[_id]
	if type(_entry) == "table" then
		_entry.pl = _text
	end
end
return localization
