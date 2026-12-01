local localization = {
	mod_name = {
		en = "Dupe Checker",
	},
	mod_description = {
		en = "Counts exact weapon Mk copies owned by the current character. Strict mode compares complete rolls; Curio matching is unchanged.",
	},

	badge_none = {
		en = "N/A",
	},

	show_singles = {
		en = "Mark items you own one or none of",
	},
	show_singles_description = {
		en = "Badge every card, including the x1 you own a single copy of and the " ..
			"N/A a vendor is offering you nothing of. On by default. Turn it off " ..
			"and the badge only ever appears on something you already have a copy " ..
			"of, so an empty corner means the item is new to you.",
	},

	strict_match = {
		en = "Match blessings and perks too",
	},
	strict_match_description = {
		en = "Default: count all copies of the exact Mk. Enable strict mode to match stat rolls, perks and blessings as well. Curio matching is unchanged.",
	},

	badge_color = {
		en = "Badge colour",
	},
	badge_color_description = {
		en = "Colour of the x2 / x3 text on the card.",
	},

	scale_color = {
		en = "Brighten with count",
	},
	scale_color_description = {
		en = "Dim the badge on an x2 and brighten it as the pile grows, so the " ..
			"worst offenders stand out. Off by default, which draws every badge " ..
			"in exactly the colour set below. Your hue and opacity are kept " ..
			"either way -- only brightness changes.",
	},

	color_r = {
		en = "Red",
	},
	color_g = {
		en = "Green",
	},
	color_b = {
		en = "Blue",
	},
	color_a = {
		en = "Opacity",
	},
	color_a_description = {
		en = "0 is invisible, 255 is fully opaque.",
	},
}


-- JPL-POLISH-MENU-OVERRIDES
local _jpl_pl = {
	["badge_color"] = "Kolor plakietki",
	["badge_color_description"] = "Kolor tekstu x2 / x3 na karcie.",
	["badge_none"] = "N/A",
	["color_a"] = "Krycie",
	["color_a_description"] = "0 = niewidoczne, 255 = całkowicie nieprzezroczyste.",
	["color_b"] = "Niebieski",
	["color_g"] = "Zielony",
	["color_r"] = "Czerwony",
	["mod_description"] = "Liczba fizycznych egzemplarzy dokladnie tego samego Mk aktualnej postaci. Tryb scisly porownuje pelne konfiguracje. Curio bez zmian.",
	["mod_name"] = "Sprawdzanie duplikatów",
	["scale_color"] = "Rozjaśniaj wraz z liczbą",
	["scale_color_description"] = "Przyciemnia plakietkę dla x2 i stopniowo ją rozjaśnia wraz ze wzrostem liczby kopii, aby największe duplikaty bardziej się wyróżniały. Domyślnie wyłączone - wtedy wszystkie plakietki mają dokładnie ustawiony niżej kolor. Odcień i przezroczystość są zachowane; zmienia się tylko jasność.",
	["show_singles"] = "Oznaczaj przedmioty, których masz jedną sztukę lub nie masz żadnej",
	["show_singles_description"] = "Oznaczaj każdą kartę, także x1 dla pojedynczej posiadanej kopii oraz N/A dla oferty, której nie masz. Domyślnie włączone. Po wyłączeniu plakietka pojawia się tylko na przedmiotach, których kopię już posiadasz, więc pusty róg oznacza nowy przedmiot.",
	["strict_match"] = "Porównuj także błogosławieństwa i atuty",
	["strict_match_description"] = "Domyslnie licz wszystkie fizyczne kopie dokladnie tego samego Mk. Tryb scisly porownuje rowniez statystyki, perki i blogoslawienstwa. Curio bez zmian.",
}
for _id, _text in pairs(_jpl_pl) do
	local _entry = localization[_id]
	if type(_entry) == "table" then
		_entry.pl = _text
	end
end
return localization
