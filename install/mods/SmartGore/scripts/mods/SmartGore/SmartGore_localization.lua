local mod = get_mod("SmartGore")
local prefix = "SmartGore/scripts/mods/SmartGore/"
local Sources = mod:io_dofile(prefix .. "SmartGore_sources")
local Catalog = mod:io_dofile(prefix .. "SmartGore_effect_catalog")
if type(Sources)~="table" or type(Sources.order)~="table" then
    error("SmartGore: missing source catalog")
end
if type(Catalog)~="table" then Catalog={} end
local function escaped(text)
    if type(text) ~= "string" then return "" end
    return (string.gsub(text, "%%", "%%%%"))
end
local function family_label(name)
    if type(name) ~= "string" then return "" end
    return name:gsub("^Melee:", "Broń biała:")
               :gsub("^Ranged:", "Broń dystansowa:")
               :gsub("^Umiejetnosci:", "Umiejętności:")
end
local loc = {
    mod_name={en="SmartGore",pl="SmartGore"},
    main_settings_v216={en="Main settings",pl="Ustawienia główne"},
    family_settings_v216={en="Weapon profiles",pl="Profile broni"},
    selected_family_v216={en="Choose a weapon family to configure",pl="Wybierz rodzinę broni do konfiguracji"},
    mod_description={
        en="Stronger but bounded blood splashes and native dismemberment. Extra blood is client-only, confirmed kills only.",
        pl="Więcej krwi i rozczłonkowań z limitami wydajności. Dodatkowa krew jest lokalna, tylko przy potwierdzonych zabójstwach.",
    },
    gore_style_v217={en="Gore style (weapon-weighted probabilities)",pl="Styl gore (szanse zależne od broni)"},
    gore_style_classic_v217={en="Classic (lower effect probability)",pl="Klasyczny (mniejsza szansa efektu)"},
    gore_style_vivid_v217={en="Vivid (moderate effect probability)",pl="Wyrazisty (umiarkowana szansa efektu)"},
    gore_style_cinematic_v217={en="Cinematic (full configured chance; default)",pl="Filmowy (pełna ustawiona szansa; domyślny)"},
    blood_chance_v225={en="Extra blood chance (base %% per eligible kill; default 35)",
        pl="Szansa dodatkowej krwi (bazowa %% przy zabójstwie; 35)"},
    gib_relative_to_blood_v225={en="Gib chance as %% of blood chance (default 50)",
        pl="Szansa rozczłonkowania jako %% szansy krwi (domyślnie 50)"},
    blood_splatter_v217={en="Extra native blood splashes on your kills",pl="Dodatkowe natywne rozbryzgi krwi przy twoich zabójstwach"},
    blood_max_per_second_v217={en="Blood splashes per second (0-4)",pl="Rozbryzgi krwi na sekundę (0-4)"},
    gore_enabled_v215={en="SmartGore: ON / OFF",pl="SmartGore: ON / OFF"},
    enable_for_teammates={en="Include squadmate kills (default OFF)",pl="Uwzględniaj zabójstwa drużyny (domyślnie OFF)"},
    enable_for_owned_companions={en="Include kills by your own dog/skull (native verified only)",
        pl="Zabójstwa twojego psa/czaszki (tylko natywnie potwierdzone)"},
    enable_on_ragdoll_hits={en="Modify corpse hit presentation (optional)",pl="Dodatkowe efekty trafień zwłok (domyślnie OFF)"},
    allow_area_gore_v215={en="Area/chain kills: ON / OFF",pl="Zabójstwa obszarowe i łańcuchowe: ON / OFF"},
    allow_dot_gore={en="Delayed damage (DOT): ON / OFF (default OFF)",pl="Obrażenia okresowe (DOT): ON / OFF (domyślnie OFF)"},
    max_effects_per_second_v215={en="Max extra gore effects per second",pl="Maks. dodatkowych efektów na sekundę"},
    max_effects_per_frame={en="Max extra gore effects per frame",pl="Maks. dodatkowych efektów na klatkę"},
    add_extra_vfx={en="Optional shared VFX",pl="Opcjonalne wspólne VFX"},
    log_mode={en="Logging",pl="Logowanie"},
    summary={en="One-minute summaries",pl="Podsumowanie co minutę"},
    verbose={en="Detailed, rate-limited",pl="Szczegóły z limitem"},
    off={en="OFF",pl="OFF"},
    use_global={en="Use shared VFX",pl="Użyj wspólnego VFX"},
    group_melee={en="Melee category (ON by default)",pl="Bron biala (domyslnie ON)"},
    group_ranged={en="Ranged weapons (ON by default)",pl="Bron dystansowa (domyslnie ON)"},
    group_grenade={en="Grenades (ON by default)",pl="Granaty (domyslnie ON)"},
    group_psyker={en="Psyker (ON by default)",pl="Psyker (domyslnie ON)"},
    group_ability={en="Class abilities (ON by default)",pl="Umiejetnosci (domyslnie ON)"},
    families_melee={en="Melee: individual weapon families",pl="Bron biala: poszczegolne rodziny"},
    families_ranged={en="Ranged: individual weapon families",pl="Bron dystansowa: poszczegolne rodziny"},
    families_grenade={en="Grenades: individual families",pl="Granaty: poszczegolne rodziny"},
    families_psyker={en="Psyker: staves, blitz and powers",pl="Psyker: kostury, blitz i zdolnosci"},
    families_ability={en="Other class abilities",pl="Umiejetnosci pozostalych klas"},
}
local category_localization = {
    melee={en="Melee weapons: ON / OFF",pl="Broń biała: ON / OFF"},
    ranged={en="Ranged weapons: ON / OFF",pl="Broń dystansowa: ON / OFF"},
    grenade={en="Grenades: ON / OFF",pl="Granaty: ON / OFF"},
    psyker={en="Psyker: ON / OFF",pl="Psyker: ON / OFF"},
    ability={en="Class abilities: ON / OFF",pl="Umiejętności: ON / OFF"},
}
for category, translation in pairs(category_localization) do
    loc["category_"..category.."_enabled_v215"] = translation
end
local label = {
    enabled_v215={en="Enable this family (ON / OFF)",pl="Włącz rodzinę (ON / OFF)"},
    intensity_v215={en="Gore intensity 1-5",pl="Intensywność gore (1-5)"},
    chance_v215={en="Base kill chance (%%)",pl="Podstawowa szansa przy zabójstwie (%%)"},
    critical_bonus_v215={en="Critical strike bonus (percentage points)",pl="Premia za trafienie krytyczne (punkty proc.)"},
    weakspot_bonus_v215={en="Weakspot bonus (percentage points)",pl="Premia za trafienie w słaby punkt (punkty proc.)"},
    gib_push_v215={en="Gib push multiplier",pl="Mnożnik odrzutu fragmentów"},
    ragdoll_push_v215={en="Ragdoll push multiplier",pl="Mnożnik odrzutu ciała"},
    gib_type={en="Optional native gib type override",pl="Opcjonalny typ rozczłonkowania"},
    vfx={en="Optional extra VFX",pl="Opcjonalne dodatkowe VFX"},
    sfx={en="Optional extra SFX",pl="Opcjonalne dodatkowe SFX"},
    allow_area_v215={en="Area/chain attacks: ON / OFF",pl="Ataki obszarowe i łańcuchowe: ON / OFF"},
    allow_dot={en="Delayed damage (DOT): ON / OFF",pl="Obrażenia DOT: ON / OFF"},
}
for _, family in ipairs(Sources.order) do
    local root = "family_" .. family
    local metadata = Sources.families[family]
    loc[root] = {en=escaped(metadata.en),pl=escaped(family_label(metadata.pl))}
    loc["select_family_"..family] = {
        en=escaped(metadata.en),pl=escaped(family_label(metadata.pl)),
    }
    for suffix, translation in pairs(label) do loc[root.."_"..suffix] = translation end
    local variants = {
        light={en="Light attacks",pl="Ataki lekkie"},
        heavy={en="Heavy attacks",pl="Ataki ciężkie"},
        special={en="Special attacks",pl="Ataki specjalne"},
        charged={en="Charged attacks",pl="Ataki naładowane"},
        unknown={en="Unclassified attacks (default OFF)",pl="Ataki nierozpoznane (domyślnie OFF)"},
    }
    for variant, text in pairs(variants) do
        loc[root.."_"..variant.."_enabled_v215"] = text
    end
end
local gib_ok,GibbingSettings=pcall(require,"scripts/settings/gibbing/gibbing_settings")
if not gib_ok or type(GibbingSettings)~="table" then GibbingSettings={} end
for key,value in pairs(GibbingSettings.gibbing_types or {}) do
    for _,name in ipairs({key,value}) do
        if type(name)=="string" and not loc[name] then loc[name]={en=escaped(name),pl=escaped(name)} end
    end
end
local names={}
for name in pairs(Catalog) do names[#names+1]=name end
table.sort(names)
for index,name in ipairs(names) do
    loc["fx_"..index]={en=escaped(Catalog[name].name or name),pl=escaped(Catalog[name].name or name)}
    if not loc[name] then loc[name]={en=escaped(name),pl=escaped(name)} end
end
return loc
