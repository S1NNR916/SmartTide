local localization = {
	mod_title = {
		en = "Loading Bar",
	},
	mod_description = {
		en = "Adds a progress bar at the bottom of Darktide's loading screens, including the wait in the Valkyrie. Progress is anchored to real loading milestones and package counts, and calibrated against your own past load times.",
	},
	lb_enabled = {
		en = "Show loading bar",
	},
	lb_style = {
		en = "Bar style",
	},
	lb_style_heavy = {
		en = "Ornate (matches XP bar)",
	},
	lb_style_simple = {
		en = "Slim",
	},
	lb_style_fallback = {
		en = "Plain (no textures)",
	},
	lb_show_reason = {
		en = "Show wait reason above bar",
	},
	lb_show_percentage = {
		en = "Show percentage",
	},
	lb_scale = {
		en = "Bar scale",
	},
	lb_bottom_margin = {
		en = "Distance from bottom",
	},
	lb_hide_spinner = {
		en = "Hide corner loading spinner",
	},
	lb_hide_wait_text = {
		en = "Hide corner wait text",
	},
	cmd_recalibrate = {
		en = "Reset Loading Bar's learned load timings",
	},
	notify_recalibrated = {
		en = "Loading Bar: learned timings cleared.",
	},
}


-- JPL-POLISH-MENU-OVERRIDES
local _jpl_pl = {
	["cmd_recalibrate"] = "Wyzeruj wyuczone czasy ładowania",
	["lb_bottom_margin"] = "Odległość od dolnej krawędzi",
	["lb_enabled"] = "Pokaż pasek ładowania",
	["lb_hide_spinner"] = "Ukryj narożny wskaźnik ładowania",
	["lb_hide_wait_text"] = "Ukryj narożny tekst oczekiwania",
	["lb_scale"] = "Skala paska",
	["lb_show_percentage"] = "Pokaż procent",
	["lb_show_reason"] = "Pokaż powód oczekiwania nad paskiem",
	["lb_style"] = "Styl paska",
	["lb_style_fallback"] = "Prosty (bez tekstur)",
	["lb_style_heavy"] = "Ozdobny (jak pasek XP)",
	["lb_style_simple"] = "Smukły",
	["mod_description"] = "Dodaje pasek postępu u dołu ekranów ładowania Darktide, także podczas oczekiwania w Valkyrie. Postęp opiera się na rzeczywistych etapach ładowania i liczbie pakietów oraz jest kalibrowany na podstawie wcześniejszych czasów ładowania.",
	["mod_title"] = "Pasek ładowania",
	["notify_recalibrated"] = "Pasek ładowania: wyuczone czasy zostały wyczyszczone.",
}
for _id, _text in pairs(_jpl_pl) do
	local _entry = localization[_id]
	if type(_entry) == "table" then
		_entry.pl = _text
	end
end
return localization
