return {
    penance_build_mode = {en = "Managed build policy", pl = "Tryb zarządzanego buildu"},
    penance_build_mode_description = {
        en = "AUTO_MAINTAIN is the default: maintain active or inactive managed presets without switching. MANUAL prepares a proposal and waits for Apply. AUTO_SWITCH_MANAGED explicitly permits native activation in the hub after validation and readback. AUTO_ADAPT_ACTIVE also permits editing the selected managed preset. Never changes ordinary saved builds; during missions changes remain pending. Compatible unfinished weapon Mastery is preferred by default; manual slot pins are respected.",
        pl = "Domyślny AUTO_MAINTAIN aktualizuje aktywny lub nieaktywny preset Pokuty bez przełączania. MANUAL przygotowuje propozycję i czeka na Zastosuj. AUTO_SWITCH_MANAGED zezwala na natywne włączenie w hubie po walidacji i odczycie wyniku. AUTO_ADAPT_ACTIVE dodatkowo zezwala na zmianę aktywnego zarządzanego presetu. Zwykłe zapisane buildy pozostają nietknięte; w misji zmiany czekają. Domyślnie preferuje zgodną broń z nieukończonym Mastery; zachowuje ręcznie przypięte sloty.",
    },
    penance_mode_manual = {en = "MANUAL - apply prepared changes on request", pl = "MANUAL - zastosuj na żądanie"},
    penance_mode_maintain = {en = "AUTO_MAINTAIN - maintain without switching", pl = "AUTO_MAINTAIN - aktualizuj bez przełączania"},
    penance_mode_switch = {en = "AUTO_SWITCH_MANAGED - activate in hub", pl = "AUTO_SWITCH_MANAGED - aktywuj w hubie"},
    penance_mode_adapt = {en = "AUTO_ADAPT_ACTIVE - adapt selected managed build", pl = "AUTO_ADAPT_ACTIVE - adaptuj aktywny zarządzany build"},
    penance_apply_prepared = {en = "Apply prepared managed build", pl = "Zastosuj przygotowany build Pokuty"},
    penance_apply_prepared_description = {en = "Apply the prepared inactive build in MANUAL mode while in the hub. Does not activate a preset or change an ordinary build.", pl = "Zastosuj przygotowany nieaktywny build w trybie MANUAL w hubie. Nie aktywuje presetu ani nie zmienia zwykłego buildu."},
    penance_allow_weapon_changes = {
        en = "Change weapons in the Pokuty preset",
        pl = "Zmiana broni w secie",
    },
    penance_allow_weapon_changes_description = {
        en = "ON by default: prefer owned compatible weapons from unfinished native Mastery families, without sacrificing achievable selected penances or changing manual pins. Keep suitable unfinished weapons until completion; if none can progress, keep valid equipment. Turn OFF to preserve weapon slots.",
        pl = "Domyślnie włączone: preferuje posiadaną zgodną broń z nieukończonym natywnym Mastery, bez utraty dostępnych pokut ani zmiany ręcznie przypiętych slotów. Zachowuje odpowiednią broń do ukończenia Mastery; gdy nie ma kolejnej zgodnej rodziny, zachowuje wyposażenie. Wyłącz, aby zachować sloty broni.",
    },
    veteran_accuracy_finish_enabled = {en = "Veteran: finish 90%% accuracy / zero ammo", pl = "Veteran: finalizacja pokuty 90%% celności / zero amunicji"},
    veteran_accuracy_finish_enabled_description = {
        en = "Track native shot and miss counters for the unfinished Veteran penance on a managed Pokuty loadout, Heresy or higher. Show a local extraction reminder. Active assistance is a separate opt-in.",
        pl = "Śledzi natywne liczniki strzałów i pudeł dla nieukończonej pokuty Weterana na zarządzanym zestawie Pokuty od poziomu Heresy. Wyświetla lokalne przypomnienie przy ekstrakcji. Aktywna pomoc wymaga osobnego włączenia.",
    },
    veteran_accuracy_active_assist = {en = "Veteran accuracy: assist with single shots", pl = "Celność Weterana: pomoc przy pojedynczych strzałach"},
    veteran_accuracy_active_assist_description = {
        en = "Off by default. SmartAiming may fire one supported single hitscan shot at the hostile on your current line of sight when the native stats agree and one miss still leaves an accuracy margin. At extraction, use the finale keybind to continue this assistance. Reload and weapon choice stay with the player and existing controls.",
        pl = "Domyślnie wyłączone. SmartAiming może oddać jeden obsługiwany strzał trafiający natychmiast we wroga na bieżącej linii celowania, jeśli natywne liczniki są zgodne, a jedno pudło zachowa zapas celności. Przy ekstrakcji użyj skrótu finałowego, aby kontynuować pomoc. Przeładowanie i wybór broni pozostają pod kontrolą gracza i istniejących mechanizmów.",
    },
    veteran_accuracy_arm_finale = {en = "Arm Veteran accuracy finale", pl = "Uzbrój finał pokuty celności Weterana"},
    veteran_accuracy_arm_finale_description = {
        en = "During a native escape objective, enable the finale reminder and continue active assistance if that option is enabled. Shooting still requires a verified useful in-game target.",
        pl = "Podczas natywnego celu ucieczki włącza przypomnienie finałowe i kontynuuje aktywną pomoc, jeśli została włączona. Do strzału nadal potrzebny jest potwierdzony cel w grze.",
    },

	smart_auto_penance_mode = {
		en = "Smart Penances (Pokuty preset + combat opportunities)",
		pl = "Smart Pokuty (set Pokuty + okazje)",
	},
	smart_auto_penance_mode_description = {
        en = "ON by default. Enables the managed Pokuty planner and verified combat opportunities. The separate build policy controls preparation and opt-in native switching/adaptation. Default AUTO_MAINTAIN updates only managed presets without switching ordinary presets. Disabling keeps every saved preset and stops new transactions. Never forces headshots or wastes ammunition.",
        pl = "Domyślnie włączone. Udostępnia planer zarządzanego presetu Pokuty i potwierdzone okazje bojowe. Osobny tryb buildu określa przygotowanie oraz opcjonalne natywne przełączanie i adaptację. Domyślny AUTO_MAINTAIN aktualizuje tylko zarządzane presety, bez przełączania zwykłych presetów. Wyłączenie zachowuje presety i blokuje nowe transakcje. Bez wymuszania headshotów i marnowania amunicji.",
    },
	mod_name = {
		en = "PenanceAdvisor",
		pl = "Doradca pokut (PenanceAdvisor)",
	},
	mod_description = {
		en = "Recommendation, dependency, and planning support for penances",
		pl = "Zalecenia, zależności i planowanie postępów pokut.",
	},
	unit_percent = {

en = "%%",
		pl = "%%",
	},
	enable_debug_mode = {
		en = "Enable Debug Mode",
		pl = "Włącz tryb diagnostyczny",
	},
	enable_debug_mode_description = {
		en = "Log additional diagnostic/triage info (candidate ids, categories, stat names) to the mod's own log for troubleshooting. Does not affect what's shown on any recommendation panel -- see \"Show Completed Matching Penances\" in Mission Board Settings for that.",
		pl = "Zapisuje dodatkowe dane diagnostyczne (identyfikatory kandydatów, kategorie i nazwy statystyk) w logu moda. Nie zmienia list rekomendacji; za ich widoczność odpowiada „Pokaż ukończone pasujące pokuty” w ustawieniach terminala misji.",
	},
	penance_overview_group = {
		en = "Penance Overview Settings",
		pl = "Przegląd pokut",
	},
	penance_overview_group_description = {
		en = "Settings for PenanceAdvisor's dependency-navigation tooltip on the Penance Overview screen.",
		pl = "Ustawienia podpowiedzi pokazujących zależności pomiędzy pokutami na ekranie przeglądu pokut.",
	},
	enable_penance_overview_tooltip = {
		en = "Show Redesigned Penance Overview Tooltips",
		pl = "Pokaż rozbudowane podpowiedzi przeglądu pokut",
	},
	enable_penance_overview_tooltip_description = {
		en = "Add clickable \"Requires/Also Requires/Leads To\" dependency lists to the Penance Overview's tooltip. Disabling reverts tooltips to native content only.",
		pl = "Dodaje do podpowiedzi pokut klikalne listy zależności „Wymaga”, „Wymaga także” i „Odblokowuje”. Wyłączenie przywraca wyłącznie natywne podpowiedzi.",
	},
	show_tooltip_also_requires = {
		en = "Include the \"Also Requires\" List In Tooltip",
		pl = "Pokaż także wymagania pośrednie w podpowiedzi",
	},
	show_tooltip_also_requires_description = {
		en = "Include the \"Also Requires\" (indirect/transient prerequisite) list in the Penance Overview tooltip.",
		pl = "Dodaje do podpowiedzi przeglądu pokut listę „Wymaga także” (pośrednie lub tymczasowe warunki wstępne).",
	},
	show_tooltip_leads_to = {
		en = "Include the \"Leads To\" List In Tooltip",
		pl = "Pokaż listę odblokowywanych pokut w podpowiedzi",
	},
	show_tooltip_leads_to_description = {
		en = "Include the \"Leads To\" (reverse-dependency) list in the Penance Overview tooltip.",
		pl = "Dodaje do podpowiedzi przeglądu pokut listę „Odblokowuje” (zależności w odwrotną stronę).",
	},
	mission_intro_group = {
		en = "Mission Intro & Tactical Overlay Settings",
		pl = "Wstęp misji i nakładka taktyczna",
	},
	mission_intro_group_description = {
		en = "Settings for PenanceAdvisor's recommendation panels on the mission intro/loading screen and the in-mission tactical overlay (Tab) HUD.",
		pl = "Ustawienia paneli PenanceAdvisor na ekranie wczytywania misji i w nakładce taktycznej podczas misji (Tab).",
	},
	enable_mission_intro_overlay = {
		en = "Show Advisor Panel In Mission Intro",
		pl = "Pokaż panel doradcy we wstępie misji",
	},
	enable_mission_intro_overlay_description = {
		en = "Show PenanceAdvisor's recommendation panel on the mission intro/loading screen.",
		pl = "Wyświetla rekomendacje PenanceAdvisor na ekranie wstępu lub ładowania misji.",
	},
	mission_intro_overlay_position = {
		en = "Mission Intro Panel Position",
		pl = "Położenie panelu we wstępie misji",
	},
	mission_intro_overlay_position_description = {
		en = "Where the recommendation panel appears on the mission intro/loading screen. Takes effect immediately.",
		pl = "Miejsce wyświetlania panelu na ekranie wstępu do misji. Zmiana działa natychmiast.",
	},
	mission_intro_panel_height_percent = {
		en = "Mission Intro Panel Height %%",
		pl = "Wysokość panelu we wstępie misji (%%)",
	},
	mission_intro_panel_height_percent_description = {
		en = "Height of the recommendation panel on the mission intro/loading screen, as a percentage of screen height. Takes effect the next time this screen is opened.",
		pl = "Wysokość panelu rekomendacji we wstępie misji jako procent wysokości ekranu. Zmiana działa po kolejnym otwarciu tego ekranu.",
	},
	mission_intro_max_penances_per_group = {
		en = "Max Limit of Penances Per Group",
		pl = "Maksymalna liczba pokut w grupie",
	},
	mission_intro_max_penances_per_group_description = {
		en = "Maximum number of penances shown per enabled group (Mission/Class/Weapon/Other) on the mission intro & tactical overlay. 0 shows all matches uncapped.",
		pl = "Maksymalna liczba pokut na włączoną grupę (misja/klasa/broń/inne) na ekranie wstępu i w nakładce taktycznej. Zero pokazuje wszystkie pasujące pokuty.",
	},
	enable_tactical_overlay_condensed_list = {
		en = "Show Advisor List In Tactical Overlay",
		pl = "Pokaż listę doradcy w nakładce taktycznej",
	},
	enable_tactical_overlay_condensed_list_description = {
		en = "Replace the tactical overlay's (Tab) Achievements tab with PenanceAdvisor's mission/class-relevant priority list instead of your manually favorited penances.",
		pl = "Zastępuje zakładkę osiągnięć nakładki taktycznej (Tab) listą pokut o najwyższym priorytecie dla misji/klasy zamiast ręcznie ulubionych pokut.",
	},
	tactical_overlay_condensed_list_size = {
		en = "In-game Overlay List Size",
		pl = "Rozmiar listy w nakładce taktycznej",
	},
	tactical_overlay_condensed_list_size_description = {
		en = "Maximum number of penances shown in the tactical overlay (Tab) list. Keeps the top-ranked entries and trims the rest from the same priority list used on the Mission Intro screen.",
		pl = "Maksymalna liczba pokut na liście nakładki taktycznej (Tab). Zachowuje pozycje o najwyższym priorytecie z tej samej listy co ekran wstępu misji.",
	},
	show_group_mission = {
		en = "Show Mission Group",
		pl = "Pokaż grupę „Misja”",
	},
	show_group_mission_description = {
		en = "Show the Mission-specific group in the mission intro and tactical overlay lists.",
		pl = "Pokazuje pokuty związane z daną misją na ekranie wstępu i w nakładce taktycznej.",
	},
	show_group_class = {
		en = "Show Character Class Group",
		pl = "Pokaż grupę klasy postaci",
	},
	show_group_class_description = {
		en = "Show the active character class's group in the mission intro and tactical overlay lists.",
		pl = "Pokazuje grupę aktywnej klasy postaci na ekranie wstępu i w nakładce taktycznej.",
	},
	show_group_weapons = {
		en = "Show Weapon Group",
		pl = "Pokaż grupę „Broń”",
	},
	show_group_weapons_description = {
		en = "Show the equipped-weapon mastery group in the mission intro and tactical overlay lists. Off by default since weapon loadout can't be changed from either screen.",
		pl = "Pokazuje grupę rozwoju biegłości wyposażonej broni na ekranie wstępu i w nakładce taktycznej. Domyślnie wyłączone, ponieważ z tych ekranów nie można zmienić wyposażenia.",
	},
	show_group_other = {
		en = "Show Other Group",
		pl = "Pokaż grupę „Inne”",
	},
	show_group_other_description = {
		en = "Show the catch-all \"Other\" group in the mission intro and tactical overlay lists.",
		pl = "Pokazuje zbiorczą grupę „Inne” na ekranie wstępu i w nakładce taktycznej.",
	},
	max_favorite_achievements_cap = {
		en = "Max Favorited Penances",
		pl = "Maksymalna liczba ulubionych pokut",
	},
	max_favorite_achievements_cap_description = {
		en = "Raise the native cap on favorited/tracked penances (vanilla default: 5, up to 20). Takes effect immediately. If another mod is also installed and sets its own cap, whichever mod applies its setting last (by mod load order) wins.",
		pl = "Zwiększa natywny limit śledzonych/ulubionych pokut (domyślnie 5, maksymalnie 20). Działa od razu. Jeśli inny mod ustawia własny limit, obowiązuje wartość ustawiona jako ostatnia według kolejności ładowania modów.",
	},
	mission_board_group = {
		en = "Mission Board Settings",
		pl = "Ustawienia terminali misji",
	},
	mission_board_group_description = {
		en = "Panel position, completed-penance display, and recommendation group visibility for the Mission Terminal, Expeditions Terminal, Havoc Terminal, and Mortis Trials recommendation overlays.",
		pl = "Położenie panelu, ukończone pokuty i widoczność grup rekomendacji dla terminali: misji, Ekspedycji, Havoc i Mortis Trials.",
	},
	show_completed_matching_penances = {
		en = "Show Completed Matching Penances",
		pl = "Pokaż ukończone pasujące pokuty",
	},
	show_completed_matching_penances_description = {
		en = "Also list already-completed penances that still match your current mission/class/weapon selection (with a checkmark) on the Mission Terminal, Expeditions, Havoc, and Mortis Trials recommendation panels. Off by default. See Character Loadout Settings for the equivalent option on the Character/Loadout screen.",
		pl = "W panelach terminali misji, Ekspedycji, Havoc i Mortis Trials wyświetla także ukończone pokuty pasujące do bieżącej misji/klasy/broni (z oznaczeniem ukończenia). Domyślnie wyłączone. Odpowiednia opcja ekranu postaci znajduje się w ustawieniach postaci/zestawu.",
	},
	mission_board_show_group_class = {
		en = "Show Character Class Group",
		pl = "Pokaż grupę klasy postaci",
	},
	mission_board_show_group_class_description = {
		en = "Show the active character class's group on the Mission Terminal, Expeditions, Havoc, and Mortis Trials recommendation panels.",
		pl = "Pokazuje grupę aktywnej klasy w panelach rekomendacji terminali misji, Ekspedycji, Havoc i Mortis Trials.",
	},
	mission_board_show_group_weapons = {
		en = "Show Weapon Group",
		pl = "Pokaż grupę „Broń”",
	},
	mission_board_show_group_weapons_description = {
		en = "Show the equipped-weapon mastery group on the Mission Terminal, Expeditions, Havoc, and Mortis Trials recommendation panels.",
		pl = "Pokazuje grupę rozwoju biegłości wyposażonej broni w panelach terminali misji, Ekspedycji, Havoc i Mortis Trials.",
	},
	mission_board_show_group_other = {
		en = "Show Other Group",
		pl = "Pokaż grupę „Inne”",
	},
	mission_board_show_group_other_description = {
		en = "Show the catch-all \"Other\" group on the Mission Terminal, Expeditions, Havoc, and Mortis Trials recommendation panels.",
		pl = "Pokazuje zbiorczą grupę „Inne” w panelach rekomendacji terminali misji, Ekspedycji, Havoc i Mortis Trials.",
	},
	mission_board_overlay_position = {
		en = "Mission Terminal Panel Position",
		pl = "Położenie panelu terminala misji",
	},
	mission_board_overlay_position_description = {
		en = "Where the recommendation panel appears on the Mission Terminal screen. Takes effect the next time you open this screen.",
		pl = "Położenie panelu rekomendacji na ekranie terminala misji. Zmiana działa przy kolejnym otwarciu.",
	},
	mission_board_panel_height_percent = {
		en = "Mission Terminal Panel Height %%",
		pl = "Wysokość panelu terminala misji (%%)",
	},
	mission_board_panel_height_percent_description = {
		en = "Height of the recommendation panel on the Mission Terminal screen, as a percentage of screen height. Takes effect the next time this screen is opened.",
		pl = "Wysokość panelu rekomendacji terminala misji w procentach wysokości ekranu. Zmiana działa przy kolejnym otwarciu.",
	},
	mission_board_show_count_panel = {
		en = "Show Mission Terminal Recommendation Count",
		pl = "Pokaż licznik rekomendacji terminala misji",
	},
	mission_board_show_count_panel_description = {
		en = "Show the compact \"N mission-specific / N total matching\" count bar on the mission-art region of the Mission Terminal screen. On by default.",
		pl = "Wyświetla mały pasek „N dla misji / N łącznie” w obszarze grafiki terminala misji. Domyślnie włączone.",
	},
	expedition_overlay_position = {
		en = "Expeditions Panel Position",
		pl = "Położenie panelu Ekspedycji",
	},
	expedition_overlay_position_description = {
		en = "Where the recommendation panel appears on the Expeditions Terminal screen. Takes effect the next time you open this screen.",
		pl = "Położenie panelu rekomendacji na ekranie terminala Ekspedycji. Zmiana działa przy kolejnym otwarciu.",
	},
	expedition_panel_height_percent = {
		en = "Expeditions Panel Height %%",
		pl = "Wysokość panelu Ekspedycji (%%)",
	},
	expedition_panel_height_percent_description = {
		en = "Height of the recommendation panel on the Expeditions Terminal screen, as a percentage of screen height. Takes effect the next time this screen is opened.",
		pl = "Wysokość panelu rekomendacji Ekspedycji w procentach wysokości ekranu. Zmiana działa przy kolejnym otwarciu.",
	},
	expedition_show_count_panel = {
		en = "Show Expeditions Recommendation Count",
		pl = "Pokaż licznik rekomendacji Ekspedycji",
	},
	expedition_show_count_panel_description = {
		en = "Show the compact \"N mission-specific / N total matching\" count bar below the mission-info sidebar on the Expeditions Terminal screen. On by default.",
		pl = "Wyświetla mały pasek „N dla misji / N łącznie” pod panelem informacji o misji w terminalu Ekspedycji. Domyślnie włączone.",
	},
	havoc_overlay_position = {
		en = "Havoc Panel Position",
		pl = "Położenie panelu Havoc",
	},
	havoc_overlay_position_description = {
		en = "Where the recommendation panel appears on the Havoc Terminal screen. Takes effect the next time you open this screen.",
		pl = "Położenie panelu rekomendacji w terminalu Havoc. Zmiana działa przy kolejnym otwarciu.",
	},
	havoc_panel_height_percent = {
		en = "Havoc Panel Height %%",
		pl = "Wysokość panelu Havoc (%%)",
	},
	havoc_panel_height_percent_description = {
		en = "Height of the recommendation panel on the Havoc Terminal screen, as a percentage of screen height. Takes effect the next time this screen is opened.",
		pl = "Wysokość panelu rekomendacji Havoc w procentach wysokości ekranu. Zmiana działa przy kolejnym otwarciu.",
	},
	havoc_show_count_panel = {
		en = "Show Havoc Recommendation Count",
		pl = "Pokaż licznik rekomendacji Havoc",
	},
	havoc_show_count_panel_description = {
		en = "Show the compact \"N mission-specific / N total matching\" count bar below the Rewards column on the Havoc Terminal screen. On by default.",
		pl = "Wyświetla mały pasek „N dla misji / N łącznie” pod kolumną nagród terminala Havoc. Domyślnie włączone.",
	},
	horde_show_count_panel = {
		en = "Show Mortis Trials Recommendation Count",
		pl = "Pokaż licznik rekomendacji Mortis Trials",
	},
	horde_show_count_panel_description = {
		en = "Show the compact \"N mission-specific / N total matching\" count bar below the Primary Objective panel on the Mortis Trials screen. On by default.",
		pl = "Wyświetla mały pasek „N dla misji / N łącznie” pod panelem celu głównego Mortis Trials. Domyślnie włączone.",
	},
	horde_panel_height_percent = {
		en = "Mortis Trials Panel Height %%",
		pl = "Wysokość panelu Mortis Trials (%%)",
	},
	horde_panel_height_percent_description = {
		en = "Height of the recommendation panel on the Mortis Trials screen, as a percentage of screen height. Takes effect the next time this screen is opened.",
		pl = "Wysokość panelu rekomendacji Mortis Trials w procentach wysokości ekranu. Zmiana działa przy kolejnym otwarciu.",
	},
	character_loadout_group = {
		en = "Character Loadout Settings",
		pl = "Postać i zestaw wyposażenia",
	},
	character_loadout_group_description = {
		en = "Completed-penance display and recommendation group visibility for the Character/Loadout screen's recommendation panel. The Mission group never appears here (there's no mission selected on this screen); the Character Class group always appears.",
		pl = "Wyświetlanie ukończonych pokut i grup rekomendacji w panelu ekranu postaci/zestawu. Grupa „Misja” nie pojawia się tutaj, ponieważ nie wybrano misji; grupa klasy postaci zawsze jest widoczna.",
	},
	character_show_completed_matching_penances = {
		en = "Show Completed Matching Penances",
		pl = "Pokaż ukończone pasujące pokuty postaci",
	},
	character_show_completed_matching_penances_description = {
		en = "Also list already-completed penances that still match your active class/weapon loadout (with a checkmark) on the Character/Loadout recommendation panel. Off by default. Separate from the equivalent Mission Board Settings option.",
		pl = "Na ekranie postaci/zestawu pokazuje także wykonane pokuty pasujące do aktualnej klasy i broni (z oznaczeniem ukończenia). Domyślnie wyłączone; działa niezależnie od odpowiedniej opcji terminala misji.",
	},
	character_show_group_weapons = {
		en = "Show Weapon Group",
		pl = "Pokaż grupę „Broń”",
	},
	character_show_group_weapons_description = {
		en = "Show the equipped-weapon mastery group on the Character/Loadout recommendation panel.",
		pl = "Pokazuje grupę rozwoju biegłości wyposażonej broni w panelu rekomendacji postaci/zestawu.",
	},
	character_show_group_other = {
		en = "Show Other Group",
		pl = "Pokaż grupę „Inne”",
	},
	character_show_group_other_description = {
		en = "Show the catch-all \"Other\" group on the Character/Loadout recommendation panel.",
		pl = "Pokazuje zbiorczą grupę „Inne” w panelu rekomendacji postaci/zestawu.",
	},
	character_panel_height_percent = {
		en = "Character Loadout Panel Height %%",
		pl = "Wysokość panelu postaci/zestawu (%%)",
	},
	character_panel_height_percent_description = {
		en = "Height of the recommendation panel on the Character/Loadout screen, as a percentage of screen height. Takes effect the next time this screen is opened.",
		pl = "Wysokość panelu rekomendacji postaci/zestawu jako procent wysokości ekranu. Zmiana działa po kolejnym otwarciu.",
	},
	penance_advisor_panel_position_center = {
		en = "Centered",
		pl = "Środek",
	},
	penance_advisor_panel_position_top_center = {
		en = "Top Center",
		pl = "Góra - środek",
	},
	penance_advisor_panel_position_top_left = {
		en = "Top Left",
		pl = "Góra - lewa strona",
	},
	penance_advisor_panel_position_left_center = {
		en = "Left Middle",
		pl = "Środek po lewej",
	},
	penance_advisor_panel_position_top_right = {
		en = "Top Right",
		pl = "Góra - prawa strona",
	},
	penance_advisor_panel_position_right_center = {
		en = "Right Middle",
		pl = "Środek po prawej",
	},
	penance_advisor_reward_titles = {
		en = "a character title",
		pl = "tytuł postaci",
	},
	penance_advisor_reward_outfits = {
		en = "an outfit",
		pl = "strój",
	},
	penance_advisor_reward_frames = {
		en = "a frame",
		pl = "ramkę",
	},
	penance_advisor_reward_insignias = {
		en = "an insignia",
		pl = "insygnium",
	},
	penance_advisor_reward_weapon_cosmetic = {
		en = "a weapon cosmetic",
		pl = "wygląd broni",
	},
	penance_advisor_reward_emotes = {
		en = "an emote",
		pl = "emotkę",
	},
	penance_advisor_reward_stances = {
		en = "a stance",
		pl = "postawę",
	},
	penance_advisor_reward_other = {
		en = "a reward",
		pl = "nagrodę",
	},
	penance_advisor_reward_weapons = {
		en = "a weapon",
		pl = "broń",
	},
	penance_advisor_rationale_with_progress = {
		en = "Unlocks %s, %d%% complete.",
		pl = "Odblokowuje %s, ukończono %d%%.",
	},
	penance_advisor_rationale_no_progress = {
		en = "Unlocks %s.",
		pl = "Odblokowuje %s.",
	},
	penance_advisor_rationale_progress_only = {
		en = "%d%% complete.",
		pl = "Ukończono %d%%.",
	},
	penance_advisor_rationale_completed = {
		en = "Already completed.",
		pl = "Już ukończono.",
	},
	penance_advisor_rationale_debug_suffix = {
		en = "%s (score: %d)",
		pl = "%s (ocena: %d)",
	},
	penance_advisor_rationale_locked_prefix = {
		en = "Locked. %s",
		pl = "Zablokowane. %s",
	},
	penance_advisor_requires_header = {
		en = "Requires:",
		pl = "Wymaga:",
	},
	penance_advisor_transient_prereqs_header = {
		en = "Also Requires:",
		pl = "Wymaga także:",
	},
	penance_advisor_leads_to_header = {
		en = "Leads to:",
		pl = "Odblokowuje:",
	},

penance_advisor_mission_count_dual = {
		en = "Penances: %d mission-specific / %d total matching",
	pl = "Pokuty: %d związanych z misją / %d pasujących łącznie",
},
	penance_advisor_mission_count_none = {
		en = "No matching penances",
		pl = "Brak pasujących pokut",
	},
	penance_advisor_mission_hotkey_label_show = {
		en = "Show Penances",
		pl = "Pokaż pokuty",
	},
	penance_advisor_mission_hotkey_label_hide = {
		en = "Hide Penances",
		pl = "Ukryj pokuty",
	},
	penance_advisor_overlay_empty = {
		en = "No penances match this mission selection.",
		pl = "Żadna pokuta nie pasuje do wybranej misji.",
	},
	penance_advisor_character_overlay_empty = {
		en = "No matching class or weapon penances right now.",
		pl = "Brak obecnie pasujących pokut klasy lub broni.",
	},
	penance_advisor_overlay_title = {
		en = "Penance Advisor",
		pl = "Pokuty",
	},
	penance_advisor_overlay_group_mission = {
		en = "Mission Penances",
		pl = "Pokuty misji",
	},
	penance_advisor_overlay_group_class = {
		en = "%s Penances",
		pl = "Pokuty: %s",
	},
	penance_advisor_overlay_group_class_fallback = {
		en = "Class",
		pl = "Klasa",
	},
	penance_advisor_overlay_group_weapon = {
		en = "Weapon Penances",
		pl = "Pokuty broni",
	},
	penance_advisor_overlay_group_other = {
		en = "Other Penances",
		pl = "Pozostałe pokuty",
	},

penance_advisor_overlay_title_with_count = {
		en = "Penance Advisor (%d)",
	pl = "Pokuty (%d)",
},

penance_advisor_overlay_group_count_suffix = {
		en = "%s (%d)",
	pl = "%s (%d)",
},
	reward_weight_group = {
		en = "Priority Score Weight Tuning",
		pl = "Wagi priorytetów rekomendacji",
	},
	reward_weight_group_description = {
		en = "Tune how much each reward type, and near-complete progress, contributes to a penance's recommendation priority (0-100). Takes effect the next time Penance Overview's cache rebuilds (e.g. reopening the screen).",
		pl = "Określ wpływ każdego typu nagrody i niemal ukończonych pokut na priorytet rekomendacji (0-100). Zmiana działa po przebudowaniu pamięci podręcznej przeglądu pokut, np. po ponownym otwarciu ekranu.",
	},
	reward_weight_titles = {
		en = "Priority Weight: Title Rewards",
		pl = "Priorytet: tytuły postaci",
	},
	reward_weight_outfits = {
		en = "Priority Weight: Outfit Rewards",
		pl = "Priorytet: stroje",
	},
	reward_weight_frames = {
		en = "Priority Weight: Frame Rewards",
		pl = "Priorytet: ramki",
	},
	reward_weight_insignias = {
		en = "Priority Weight: Insignia Rewards",
		pl = "Priorytet: insygnia",
	},
	reward_weight_weapon_cosmetics = {
		en = "Priority Weight: Weapon Cosmetic Rewards",
		pl = "Priorytet: wygląd broni",
	},
	reward_weight_weapon_cosmetics_description = {
		en = "Weight for weapon skins and trinkets -- a cosmetic reskin of a weapon you already own, not a new weapon unlock. See Weapon Rewards above for actual new-weapon unlocks.",
		pl = "Waga skórek i ozdób broni - zmian wyglądu już posiadanej broni, a nie odblokowania nowej broni. Nowe bronie opisuje grupa nagród za broń.",
	},
	reward_weight_emotes = {
		en = "Priority Weight: Emote Rewards",
		pl = "Priorytet: emotki",
	},
	reward_weight_stances = {
		en = "Priority Weight: Stance Rewards",
		pl = "Priorytet: postawy",
	},
	reward_weight_other = {
		en = "Priority Weight: Other",
		pl = "Priorytet: inne nagrody",
	},
	near_complete_threshold_percent = {
		en = "Near-Complete Threshold %%",
		pl = "Próg niemal ukończonej pokuty (%%)",
	},
	near_complete_threshold_percent_description = {
		en = "Progress percentage at or above which a penance counts as \"near-complete\" and receives the Near-Complete Bonus Weight below.",
		pl = "Procent postępu, od którego pokuta jest traktowana jako niemal ukończona i dostaje poniższą premię priorytetu.",
	},
	near_complete_bonus_weight = {
		en = "Near-Complete Bonus Weight",
		pl = "Premia priorytetu za niemal ukończoną pokutę",
	},
	near_complete_bonus_weight_description = {
		en = "Priority points added to a penance's score once it reaches the Near-Complete Threshold %% above (0 = no bonus, matching prior behavior). Added flat, the same way each reward group's weight is added.",
		pl = "Liczba punktów priorytetu dodawana, gdy pokuta osiągnie powyższy próg (%%). Zero wyłącza premię. Punkty są dodawane bezpośrednio, podobnie jak wagi poszczególnych grup nagród.",
	},
}
