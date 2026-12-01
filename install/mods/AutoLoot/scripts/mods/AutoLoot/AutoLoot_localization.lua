local localization = {
	mod_name = {
		en = "Auto Loot",
	},
	mod_description = {
		en = "Automatically picks up crafting materials and other loot.",
	},
	pickup_stimms = {
		en = "Automatically pick up stimms"
	},
	pickup_stimms_description = {
		en = "Only picks up stimms if you don't already have one"
	},
	pickup_ammo = {
		en = "Automatically pick up ammo"
	},
	auto_use_deployed_ammo = {
		en = "Use deployed ammo crate automatically at critical ammo",
	},
	auto_use_deployed_ammo_description = {
		en = "Uses at most one charge per deployed crate when about two thirds of your ammo is missing.",
	},
	critical_teammate_ammo_ping = {
		en = "Ping nearby ammo once for a teammate at <=25%% ammo",
	},
	critical_teammate_ammo_ping_description = {
		en = "Informational only. Never overrides your own AutoLoot decision; 60 s cooldown per teammate.",
	},
	pickup_materials = {
		en = "Automatically pick up crafting materials"
	},
	pickup_expedition_materials = {
		en = "Automatically pick up expedition materials"
	},
	open_chests = {
		en = "Automatically open chests"
	},
	pickup_crates = {
		en = "Automatically pick up deployable crates"
	},
	pickup_crates_description = {
		en = "Only picks up crates if you don't already have one"
	},
	pickup_grenades = {
		en = "Automatically pick up grenades"
	},
	grenades_threshold = {
		en = "Grenade pickup threshold"
	},
	grenades_threshold_description = {
		en = "Threshold of minimum remaining grenades to auto-loot grenades"
	},
	grenadesammo_group = {
		en = "Grenades/Ammo"
	},
}


-- JPL-POLISH-MENU-OVERRIDES
local _jpl_pl = {
	["grenades_threshold"] = "Próg podnoszenia granatów",
	["grenades_threshold_description"] = "Minimalna liczba pozostałych granatów, poniżej której granaty są podnoszone automatycznie.",
	["grenadesammo_group"] = "Granaty / amunicja",
	["mod_description"] = "Automatycznie podnosi materiały rzemieślnicze i inne łupy.",
	["mod_name"] = "Automatyczne zbieranie",
	["open_chests"] = "Automatycznie otwieraj skrzynie",
	["pickup_ammo"] = "Automatycznie podnoś amunicję",
	["auto_use_deployed_ammo"] = "Automatycznie używaj rozstawionej skrzynki ammo",
	["auto_use_deployed_ammo_description"] = "Maks. 1 automatyczny ładunek z danej skrzynki, gdy brakuje ok. 65%% amunicji.",
	["critical_teammate_ammo_ping"] = "Pinguj ammo dla teammate'a z <=25%% ammo",
	["critical_teammate_ammo_ping_description"] = "Tylko informacja: nie blokuje własnego AutoLootu; maks. 1 ping / teammate / 60 s.",
	["pickup_crates"] = "Automatycznie podnoś skrzynki do rozstawienia",
	["pickup_crates_description"] = "Podnosi skrzynkę tylko wtedy, gdy nie masz już żadnej.",
	["pickup_expedition_materials"] = "Automatycznie podnoś materiały ekspedycyjne",
	["pickup_grenades"] = "Automatycznie podnoś granaty",
	["pickup_materials"] = "Automatycznie podnoś materiały rzemieślnicze",
	["pickup_stimms"] = "Automatycznie podnoś stymy",
	["pickup_stimms_description"] = "Podnosi stym tylko wtedy, gdy nie masz już żadnego.",
}
for _id, _text in pairs(_jpl_pl) do
	local _entry = localization[_id]
	if type(_entry) == "table" then
		_entry.pl = _text
	end
end
return localization
