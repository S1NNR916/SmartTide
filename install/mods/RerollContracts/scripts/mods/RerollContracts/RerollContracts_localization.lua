-- File: RerollContracts/scripts/mods/RerollContracts/RerollContracts_localization.lua
return {
    mod_name = { en = "Reroll Contracts", pl = "Automatyczna wymiana kontraktów" },
    mod_description = {
        en = "Skips directly to Melk's weekly contracts and can automatically replace selected contract types, including an all-character pass automatically at character selection. Only free rerolls are allowed.",
        pl = "Przechodzi bezpośrednio do tygodniowych kontraktów Melka i może automatycznie wymieniać wybrane typy zadań, dla wszystkich postaci przy wyborze postaci. Automat dopuszcza WYŁĄCZNIE darmowe rerolle (koszt 0).",
    },
    skip_contracts_mode = { en = "Open weekly contracts immediately", pl = "Przechodź bezpośrednio do kontraktów" },
    skip_contracts_mode_off = { en = "Off", pl = "Wyłączone" },
    skip_contracts_mode_skip = { en = "On", pl = "Włączone" },
    reroll_on_main_menu = { en = "Reroll all characters on character select", pl = "Wymieniaj kontrakty wszystkich postaci przy wyborze postaci" },
    reroll_on_main_menu_description = {
        en = "On each entry to character selection, checks every loaded character once. Only free (zero-cost) rerolls; never pays Ordo Dockets. Stops at a paid cost.",
        pl = "Po każdym wejściu do wyboru postaci sprawdza wszystkie załadowane postacie. Wymienia wyłącznie bezpłatne kontrakty (koszt 0); natychmiast zatrzymuje wymiany, gdy backend pokaże koszt dodatni.",
    },
    max_credit_spend_per_reroll = { en = "Maximum cost of one automatic reroll", pl = "Maksymalny koszt pojedynczej automatycznej wymiany" },
    max_credit_spend_per_reroll_description = {
        en = "The mod will never automatically replace a contract whose current reroll price is above this amount. 0 means free rerolls only.",
        pl = "Mod nigdy automatycznie nie wymieni kontraktu, jeśli aktualna cena wymiany przekracza ten limit. 0 oznacza tylko darmowe wymiany.",
    },
    max_total_credit_spend_auto = { en = "Maximum total automatic spend", pl = "Maksymalny łączny wydatek automatu" },
    max_total_credit_spend_auto_description = {
        en = "Total Ordo Dockets automatic rerolls may spend per Contracts-screen visit or per all-character main-menu pass. 0 means free rerolls only. Both limits must allow a paid reroll.",
        pl = "Łączna liczba Ordo Dockets, którą automat może wydać podczas jednej wizyty na ekranie kontraktów albo jednego przebiegu wszystkich postaci. 0 oznacza tylko darmowe wymiany. Płatna wymiana musi mieścić się w obu limitach.",
    },
    notify_on_reroll = { en = "Show a notification after an automatic reroll", pl = "Pokazuj powiadomienie po automatycznej wymianie" },
    complexity_off = { en = "Off", pl = "Wyłączone" },
    complexity_easy = { en = "Easy or harder", pl = "Łatwe lub trudniejsze" },
    complexity_medium = { en = "Medium or harder", pl = "Średnie lub trudniejsze" },
    complexity_hard = { en = "Hard only", pl = "Tylko trudne" },
    collect_pickups_reroll_mode = { en = "Grimoires / Scriptures", pl = "Zbieranie ksiąg (Grimoires / Scriptures)" },
    collect_pickups_reroll_mode_description = {
        en = "Priority 1. Eligible book contracts are rerolled before other supported types.",
        pl = "Priorytet 1. Kwalifikujący się kontrakt na księgi jest wymieniany przed pozostałymi obsługiwanymi typami.",
    },
    mission_no_death_reroll_mode = { en = "Complete missions without player deaths", pl = "Misje bez śmierci graczy" },
    mission_no_death_reroll_mode_description = {
        en = "Priority 2. Rerolled only when no eligible book contract remains.",
        pl = "Priorytet 2. Wymieniany dopiero, gdy nie ma już kwalifikującego się kontraktu na księgi.",
    },
    complete_missions_reroll_mode = { en = "Complete missions", pl = "Ukończenie misji" },
    complete_missions_reroll_mode_description = {
        en = "Priority 3. Disabled by default because these contracts complete naturally during play.",
        pl = "Priorytet 3. Domyślnie wyłączone, ponieważ ten kontrakt wykonuje się naturalnie podczas gry.",
    },
    notification_collect_pickups = { en = "Contract automatically replaced: Grimoires / Scriptures.", pl = "Kontrakt został automatycznie wymieniony: zbieranie ksiąg." },
    notification_mission_no_death = { en = "Contract automatically replaced: missions without player deaths.", pl = "Kontrakt został automatycznie wymieniony: misje bez śmierci graczy." },
    notification_complete_missions = { en = "Contract automatically replaced: complete missions.", pl = "Kontrakt został automatycznie wymieniony: ukończenie misji." },
}
