local localization = {
    mod_name = { en = "Quick Mission Load" },
    mod_description = {
        en = "Preloads packages for the selected or assigned mission while waiting to enter it. Uses a fixed, bounded package warmup and optionally skips mission briefing VO and its minimum wait. Does not bypass resource or network readiness. May increase memory use.",
    },
    preload_missions = { en = "Preload missions" },
    preload_missions_description = {
        en = "Request packages for the selected or assigned mission before normal loading begins. Enabled by default. Turn this off to skip package warmup and release any packages it currently holds.",
    },
    skip_mission_briefing = { en = "Skip briefing" },
    skip_mission_briefing_description = {
        en = "Skip briefing VO and its minimum wait for fastest local entry once normal loading is ready. Enabled by default; turn off to keep warmup only. VO changes apply to the next intro: a briefing already playing finishes naturally, then any remaining minimum wait is skipped. Disabling does not restart skipped VO. The lobby gate is preserved.",
    },
}


-- JPL-POLISH-MENU-OVERRIDES
local _jpl_pl = {
	["mod_description"] = "Wstępnie ładuje pakiety wybranej lub przydzielonej misji podczas oczekiwania na wejście. Używa ograniczonego rozgrzewania pakietów i opcjonalnie pomija narrację odprawy oraz minimalny czas oczekiwania. Nie omija gotowości zasobów ani sieci. Może zwiększyć użycie pamięci.",
	["mod_name"] = "Szybkie ładowanie misji",
	["preload_missions"] = "Wstępnie ładuj misje",
	["preload_missions_description"] = "Zażądaj pakietów wybranej lub przydzielonej misji przed rozpoczęciem normalnego ładowania. Domyślnie włączone. Wyłącz, aby pominąć rozgrzewanie pakietów i zwolnić aktualnie utrzymywane pakiety.",
	["skip_mission_briefing"] = "Pomijaj odprawę",
	["skip_mission_briefing_description"] = "Pomija narrację odprawy i jej minimalny czas oczekiwania, aby wejść do misji możliwie szybko po zakończeniu zwykłego ładowania. Domyślnie włączone; wyłącz, aby pozostawić tylko wstępne ładowanie. Zmiana narracji działa od następnej odprawy: już odtwarzana dokończy się normalnie, a pozostały minimalny czas zostanie pominięty. Wyłączenie nie uruchamia ponownie pominiętej narracji. Bramka lobby pozostaje zachowana.",
}
for _id, _text in pairs(_jpl_pl) do
	local _entry = localization[_id]
	if type(_entry) == "table" then
		_entry.pl = _text
	end
end
return localization
